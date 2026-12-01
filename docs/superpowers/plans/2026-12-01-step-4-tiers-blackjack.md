# Step 4 (Enemy Tiers, Chip Denominations, Blackjack, Casino Room) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Grey/green/blue/red enemy tiers that escalate by the minute and drop chip denominations, a blackjack table that raises a weapon's starting level, an illustrated casino room that leads to both tables, and a visual pass (brighter floor, bigger redesigned gambler).

**Architecture:** Builds on Milestone 1. Tier, kind, spawn-mix, chip and blackjack numbers live in `data/`. Blackjack rules and table economy are pure modules (`src/blackjack/`) tested headless; the scenes are thin. Enemy bullets are a pooled module like the cards.

**Tech Stack:** Love2D 11.5, LuaJIT tests (`luajit tests/run.lua`), no third-party libraries.

**Spec:** `docs/superpowers/specs/2026-12-01-step-4-tiers-blackjack-design.md`

## Global Constraints

- Everything from Milestone 1 still holds: 640×360 integer-scaled canvas; pure modules (`src/core`, `src/game`, `src/blackjack`, `src/plinko/board.lua`, `data/`) never reference `love`; injected `rng`.
- Sprite sizes: grey kinds 16, green 20, blue 24, red 32 (a 16-px map at `scale = 2`), chips 8, enemy bullet 6, player 20×22 map at `scale = 2` (40×44).
- Tier stats (base, before +15% HP per minute): grey 10 HP / 40 speed / 10 dmg; green 30 / 55 / 15; blue 100 / 50 / 20; red 300 / 35 / 25, shoots every 2.5 s, bullet speed 120, bullet dmg 15.
- Chips: grey 1, green 5, blue 25, red 100 value; luck-meter fill grey 1, green 3, blue 6, red 12.
- Blackjack: stake = `floor(25 × 1.2^hands)`; dealer stands on all 17s; start-level cap 4; natural +2; pity +2 after 3 losses in a row; surrender returns `floor(stake / 2)` and counts as a loss; double pays the stake again and keeps the +1 reward.
- Dev screenshots run with `--shot` and use the separate `soulstakes-dev` save.
- Work on branch `feature/step-4`, cut from `feature/milestone-1` (PR #1 is not merged yet). Commit at the end of every task; push the branch at the end.
- Shared test helper (added to `tests/run.lua` in Task 5): `deckFrom(ranks)` returns a deck whose cards are drawn in the listed order (suit `"s"`), for scripting blackjack hands.

## Review Focus

1. **Doubling without enough chips** — Double is disabled and refused; chips never go negative. Test: `test_double_needs_chips` (Task 6).
2. **Weapon at or near the cap** — at Lv 4 the weapon can't be wagered; a natural at Lv 3 lands on 4, never 5. Tests: `test_cannot_wager_at_cap`, `test_natural_clamps_to_cap` (Task 6).
3. **Leaving blackjack mid-hand / closing the window** — the paid stake must not vanish: Back is disabled during a hand, and quitting auto-stands and settles. Test: `test_auto_finish_resolves_hand` (Task 5).
4. **Multiple aces** — A,A,9 = 21 soft; A,A,A,A,7 = 21; A,K,5 = 16 hard. Test: `test_hand_value_aces` (Task 5).
5. **Late-run load** — 400 mixed-tier enemies plus elite bullets keep 60+ FPS. Verified with `--stress` (Task 4).

---

## File structure

```
data/palette.lua        + tier and casino colors
data/sprites.lua        + floor/player redesign, 5 enemy kinds, chips, bullet, suits, casino art
data/enemies.lua        rewritten: tiers, kinds, per-minute spawn mix
data/blackjack.lua      new: stake, cap, pity numbers
src/game/spawner.lua    pickKind(t, rng) uses the mix
src/game/deal.lua       newState(weaponLevel)
src/run/enemies.lua     tier stats, shooters
src/run/bullets.lua     new: enemy bullets
src/run/chips.lua       drops by tier, value + xp
src/blackjack/rules.lua new: cards, hand values, dealing, actions, dealer play, outcome (pure)
src/blackjack/table.lua new: stake, wager checks, settlement into the save (pure)
src/save.lua            + blackjack and startLevels defaults
src/scenes/blackjack.lua new
src/scenes/casino.lua   new: illustrated room
src/scenes/menu.lua     Casino replaces Play Plinko
src/scenes/plinko.lua   Back → casino
src/scenes/run.lua      start level, bullets, chip xp
tests/test_tiers.lua tests/test_blackjack_rules.lua tests/test_blackjack_table.lua tests/test_bullets.lua
```

---

### Task 1: Visual pass — brighter floor, new palette colors, redesigned gambler

**Files:** Modify `data/palette.lua`, `data/sprites.lua`, `src/run/player.lua`, `data/balance.lua`, `src/scenes/run.lua`, `src/ui/backdrop.lua`, `tests/test_sprites.lua`

**Interfaces:**
- Produces palette chars used by later tasks: `v` #4f9a3a green, `V` #8fd16a light green, `b` #2f5fb8 blue, `B` #84aef0 light blue, `n` #4a2a18 dark wood, `N` #7a4a26 wood, `c` #3a1418 carpet, `C` #5c1f24 carpet light.
- `balance.player.radius = 8`.

- [ ] **Step 1: Failing tests** in `tests/test_sprites.lua`:

```lua
player_is_20x22_at_2x = function() local p = sprites.player; T.eq(p.scale, 2); T.eq(#p.rows, 22); T.eq(#p.rows[1], 20) end,
floor_is_brighter_but_still_dark = function()
  local sum, n = 0, 0
  for _, row in ipairs(sprites.floor.rows) do for c in row:gmatch(".") do
    local col = palette[c]; if col then sum = sum + 0.2126 * col[1] + 0.7152 * col[2] + 0.0722 * col[3]; n = n + 1 end
  end end
  local lum = sum / n; T.ok(lum >= 0.09 and lum <= 0.2, "floor luminance " .. lum)
end,
```
Remove `player = 32` from the size table (the player is now 40×44).

- [ ] **Step 2: Run — FAIL** (`luajit tests/run.lua sprites`).
- [ ] **Step 3: Implement.** Floor: base `d` stone with `k` grout lines and sparse `p`/`r` specks. Player (20×22 map): wide-brim hat (`k` with `R` band), pale face `w` with two `R` eyes, red scarf `R`/`r` trailing to one side, long coat `d` with `y` trim and buttons, a fan of three tiny cards (`w`) in the off hand, boots `k`. Draw the run floor without the 0.8 tint; backdrop tint 0.55 → 0.8. Player shadow at `y + 20`.
- [ ] **Step 4: Run — PASS.** Then `love . --scene gallery --shot 1 g.png` and look: gambler reads clearly at 40×44, floor visibly brighter, imps still pop.
- [ ] **Step 5: Commit** — `feat: brighter floor, bigger redesigned gambler, tier palette`

---

### Task 2: Tier data, spawn mix, chip denominations (pure)

**Files:** Rewrite `data/enemies.lua`; modify `src/game/spawner.lua`, `src/game/deal.lua`; test `tests/test_tiers.lua`, update `tests/test_spawner.lua`, `tests/test_deal.lua`

**Data (`data/enemies.lua`, verbatim):**
```lua
return {
  tiers = {
    grey  = { hp = 10,  speed = 40, damage = 10, radius = 6,  chip = "grey" },
    green = { hp = 30,  speed = 55, damage = 15, radius = 8,  chip = "green" },
    blue  = { hp = 100, speed = 50, damage = 20, radius = 10, chip = "blue" },
    red   = { hp = 300, speed = 35, damage = 25, radius = 13, chip = "red",
              shoot = { every = 2.5, speed = 120, damage = 15 } },
  },
  kinds = {
    imp       = { tier = "grey",  sprite = "imp" },
    imp_b     = { tier = "grey",  sprite = "imp_b", sway = { amp = 20, freq = 2 } },
    hellhound = { tier = "green", sprite = "hellhound" },
    ghost     = { tier = "green", sprite = "ghost", sway = { amp = 24, freq = 1.5 } },
    skeleton  = { tier = "blue",  sprite = "skeleton" },
    wraith    = { tier = "blue",  sprite = "wraith", sway = { amp = 28, freq = 1.2 } },
    demon     = { tier = "red",   sprite = "demon" },
  },
  -- spawn share by minute (percent per tier; kinds within a tier are picked evenly)
  mix = {
    [0] = { grey = 100 },
    [1] = { grey = 80, green = 20 },
    [2] = { grey = 60, green = 30, blue = 10 },
    [3] = { grey = 45, green = 30, blue = 18, red = 7 },
    [4] = { grey = 35, green = 30, blue = 25, red = 10 },
  },
  scaling = { hpPerMinute = 0.15 },
  spawn = { base = 1.0, perMinute = 0.8, maxAlive = 400, ringMin = 340, ringMax = 380 },
  chips = {
    grey  = { value = 1,   xp = 1 },
    green = { value = 5,   xp = 3 },
    blue  = { value = 25,  xp = 6 },
    red   = { value = 100, xp = 12 },
  },
}
```

**Interfaces:**
- `spawner.pickKind(t, rng) -> kindId` — minute = `min(floor(t/60), 4)`; pick a tier by the mix weights, then a kind of that tier evenly (kinds sorted by id for determinism).
- `spawner.kindStats(kindId) -> {tier, sprite, sway, hp, speed, damage, radius, chip, shoot}` — merges kind over its tier.
- `deal.newState(weaponLevel)` — `weaponLevel` defaults to 1.
- `deal.addChips(state, amount)` is unchanged; callers now pass the chip's `xp`.

- [ ] **Step 1: Failing tests** (`tests/test_tiers.lua`):

```lua
minute0_only_grey = function() local r = seededRng(1); for i = 1, 200 do T.eq(spawner.kindStats(spawner.pickKind(30, r)).tier, "grey") end end,
minute3_has_red = function() local r, seen = seededRng(2), {}; for i = 1, 2000 do seen[spawner.kindStats(spawner.pickKind(200, r)).tier] = true end; T.ok(seen.red and seen.blue and seen.green and seen.grey) end,
mix_shares_roughly_match = function() local r, n = seededRng(3), 0; for i = 1, 5000 do if spawner.kindStats(spawner.pickKind(250, r)).tier == "red" then n = n + 1 end end; T.ok(n > 350 and n < 650, "red " .. n) end, -- 10%
after_5_minutes_uses_minute4_mix = function() local r = seededRng(4); spawner.pickKind(400, r) end,
kind_stats_merge = function() local s = spawner.kindStats("ghost"); T.eq(s.hp, 30); T.eq(s.radius, 8); T.eq(s.sway.amp, 24); T.eq(s.chip, "green") end,
red_shoots = function() T.eq(spawner.kindStats("demon").shoot.every, 2.5) end,
every_mix_row_sums_to_100 = function() for m, row in pairs(require("data.enemies").mix) do local s = 0; for _, v in pairs(row) do s = s + v end; T.eq(s, 100, "minute " .. m) end end,
every_kind_has_a_sprite = function() local sp = require("data.sprites"); for id, k in pairs(require("data.enemies").kinds) do T.ok(sp[k.sprite], id) end end,
```
(`every_kind_has_a_sprite` stays failing until Task 3; mark it as expected-fail in the task note and confirm it passes at the end of Task 3.)
`tests/test_deal.lua`: add `new_state_takes_start_level = function() T.eq(deal.newState(3).weaponLevel, 3) end`. `tests/test_spawner.lua`: replace `pick_kind_valid` with the tier tests above.

- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS** (except `every_kind_has_a_sprite`).
- [ ] **Step 5: Commit** — `feat: enemy tier data, per-minute spawn mix, chip denominations`

---

### Task 3: Tiers in the run — sprites, stats, chip drops

**Files:** Modify `data/sprites.lua`, `src/run/enemies.lua`, `src/run/chips.lua`, `src/scenes/run.lua`; test `tests/test_chips.lua`

**Interfaces:**
- Consumes: `spawner.pickKind`, `spawner.kindStats`, `data/enemies.chips`.
- Produces: `Manager:spawn(kindId, x, y, hpMult)` (enemy gets `e.stats` from `kindStats`; `e.def` is replaced by `e.stats` everywhere); `chips.Manager:drop(x, y, color, count)` stores `value` and `xp` from `data/enemies.chips[color]`; `onCollect(value, xp)`.
- `run:onCollect(value, xp)` adds `value` to the haul and `xp` to the luck meter.

Sprites (outline = tier color, 1 px): `hellhound` 20×20 (low, four-legged, `v` outline, `r`/`R` body, `y` eyes), `ghost` 20×20 (`v` outline, `G`/`w` sheet body, `k` eyes), `skeleton` 24×24 (`b` outline, `w`/`G` bones), `wraith` 24×24 (`b` outline, `p`/`k` cloak, `B` eyes), `demon` 16×16 map at `scale = 2` (`R` outline, `r`/`d` body, `y` horns and eyes). Chips 8×8: `chip_green` (`v`/`V`), `chip_blue` (`b`/`B`), `chip_red` (`r`/`R`), same shape as `chip_grey`.

- [ ] **Step 1: Failing test** (`tests/test_chips.lua`): `drop_carries_value_and_xp` — a manager with `constRng(0.5)` drops one `"blue"` chip; its `value == 25`, `xp == 6`. Add sizes to `tests/test_sprites.lua`: `hellhound = 20, ghost = 20, skeleton = 24, wraith = 24, demon = 32, chip_green = 8, chip_blue = 8, chip_red = 8`.
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement** (spawner and enemies use kind ids; `--stress N` spawns an even mix of all kinds).  - [ ] **Step 4: Run — PASS, including `every_kind_has_a_sprite`.**
- [ ] **Step 5: Verify** — `--scene run --stress 120 --keys f1,f5` screenshot: every kind visible and distinct by outline color and size. Also `F4` at 3:00+ in a normal run shows red elites arriving (use F2 time scale).
- [ ] **Step 6: Commit** — `feat: green, blue and red enemy tiers with chip denominations`

---

### Task 4: Elite bullets

**Files:** Create `src/run/bullets.lua`; modify `src/run/enemies.lua`, `src/scenes/run.lua`, `data/sprites.lua`, `src/debug.lua`; test `tests/test_bullets.lua`

**Interfaces:**
- `bullets.aim(ex, ey, px, py, speed) -> vx, vy` (pure; zero-length → `0, speed`).
- `bullets.shooterReady(e, dt) -> boolean` (pure: counts `e.shootT` down by `dt`; when ≤ 0 resets to `e.stats.shoot.every` and returns true). Spawned shooters start with `shootT = every * (0.5 + rng() * 0.5)`.
- `bullets.new() -> b`: `b:fire(x, y, vx, vy, damage)`, `b:update(dt, player, god)` (moves, 4 s lifetime, hits the player via `player.hurt` within `player.radius + 3`), `b:draw(sprites)`.
- Enemies only fire when within 300 px of the player.
- Debug overlay line `bullets N`.
- Sprite `bullet` 6×6 (`o` core, `R` rim).

- [ ] **Step 1: Failing tests:** `aim_points_at_player` (from (0,0) to (0,100) at speed 120 → `0, 120`), `aim_zero_length_safe`, `shooter_fires_on_schedule` (every 2.5: false at 1.0 s after reset, true by 2.5 s, then resets), `bullet_hurts_player_once_then_dies` (fake player table `{x=0,y=0,radius=8,hp=100,maxHp=100,iframes=0}`; a bullet fired at it reaches it, hp drops by 15, bullet count 0).
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Verify (Review Focus 5)** — `--stress 400` with all kinds, `F5`: FPS ≥ 60 with bullets in flight; screenshot shows bullets.
- [ ] **Step 6: Commit** — `feat: red elites fire bullets`

---

### Task 5: Blackjack rules (pure)

**Files:** Create `src/blackjack/rules.lua`, `data/blackjack.lua`; test `tests/test_blackjack_rules.lua`

`data/blackjack.lua`:
```lua
return { baseStake = 25, growth = 1.2, levelCap = 4, pityAfter = 3, dealerStandsOn = 17 }
```

**Interfaces:**
- Card = `{ rank = 1..13, suit = "h"|"d"|"s"|"c" }` (1 = Ace, 11–13 = J/Q/K).
- `rules.newDeck(rng) -> cards` (52, Fisher–Yates shuffled with `rng(i)`).
- `rules.value(cards) -> total, soft` (best total ≤ 21 counting one Ace as 11 when possible; `soft` true when an Ace is counted as 11).
- `rules.isNatural(cards) -> boolean` (2 cards, total 21).
- `rules.deal(deck) -> hand` where `hand = { deck, player = {..}, dealer = {..}, phase = "player"|"done", doubled = false, outcome = nil }`; order P, D, P, D. If either has a natural, phase becomes `"done"` with outcome `"natural"` (player only), `"lose"` (dealer only) or `"push"` (both).
- `rules.canDouble(hand)` / `rules.canSurrender(hand)` — phase `"player"` and exactly 2 player cards.
- `rules.hit(hand)` — draws; bust → `"lose"`, `"done"`. Exactly 21 → auto-stand.
- `rules.stand(hand)` — dealer draws while total < `dealerStandsOn`, then compares: player > dealer or dealer bust → `"win"`; equal → `"push"`; else `"lose"`.
- `rules.double(hand)` — sets `doubled`, draws one card, then stands (or busts).
- `rules.surrender(hand)` — outcome `"surrender"`, `"done"`.
- `rules.autoFinish(hand)` — if phase is `"player"`, stands.
- Deck order matters for tests: build hands from a scripted deck with `rules.deal(deckFrom{...})` where the test helper lists cards in draw order (draw = `table.remove(deck, 1)`).

- [ ] **Step 1: Failing tests:**

```lua
test_hand_value_aces = function()
  local function v(...) local c = {}; for _, r in ipairs({...}) do c[#c + 1] = { rank = r, suit = "s" } end; return rules.value(c) end
  local t, soft = v(1, 1, 9); T.eq(t, 21); T.eq(soft, true)
  T.eq(v(1, 1, 1, 1, 7), 21); local h, s2 = v(1, 13, 5); T.eq(h, 16); T.eq(s2, false); T.eq(v(13, 12), 20)
end,
new_deck_has_52_unique = ..., natural_vs_natural_push = ..., player_natural_wins = ..., dealer_natural_loses = ...,
hit_bust_loses = ..., hit_to_21_auto_stands = ...,
dealer_hits_16_stands_17 = ..., dealer_stands_on_soft_17 = ..., dealer_bust_player_wins = ..., equal_totals_push = ...,
double_takes_one_card_then_resolves = ..., cannot_double_after_hit = ..., surrender_only_on_first_two = ...,
test_auto_finish_resolves_hand = function() local h = rules.deal(deckFrom({ 10, 9, 7, 8, 5 })); rules.autoFinish(h); T.eq(h.phase, "done"); T.ok(h.outcome) end,
```
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Commit** — `feat: blackjack rules`

---

### Task 6: Blackjack economy, save, and run start level (pure + wiring)

**Files:** Create `src/blackjack/table.lua`; modify `src/save.lua`, `src/scenes/run.lua`, `src/scenes/stats.lua`; test `tests/test_blackjack_table.lua`, update `tests/test_save.lua`

**Interfaces:**
- `save.defaults()` gains `startLevels = { deck = 1 }` and `blackjack = { hands = 0, lossStreak = 0, wins = 0 }`.
- `table.stake(save) -> integer` = `economy.price(baseStake, growth, save.blackjack.hands)`.
- `table.canWager(save, weaponId) -> ok, reason` — reasons: `"cap"` (start level ≥ `levelCap`), `"chips"` (chips < stake).
- `table.begin(save, weaponId) -> ok, paid` — deducts the stake, `hands += 1`. Refuses (no change) when `canWager` fails.
- `table.canDouble(save, hand, paid) -> boolean` — `rules.canDouble(hand)` and chips ≥ `paid`.
- `table.doDouble(save, paid) -> newPaid` — deducts `paid` again, returns `paid * 2`.
- `table.settle(save, weaponId, outcome, paid) -> levelsGained, refund` —
  win: +1 (or +2 when `lossStreak >= pityAfter`), `lossStreak = 0`, `wins += 1`; natural: +2, same resets; push: refund `paid`; lose: `lossStreak += 1`; surrender: refund `floor(paid / 2)`, `lossStreak += 1`. Start level = `min(levelCap, level + gained)`; `levelsGained` reports the clamped amount.
- Run start: `deal.newState(Game.save.startLevels.deck)`.
- Stats screen: add `Deck start level` and `Blackjack wins` rows.

- [ ] **Step 1: Failing tests:**

```lua
stake_grows = function() local s = save.defaults(); T.eq(bj.stake(s), 25); s.blackjack.hands = 2; T.eq(bj.stake(s), 36) end,
begin_pays_stake = function() local s = save.defaults(); s.chips = 100; local ok, paid = bj.begin(s, "deck"); T.eq(ok, true); T.eq(paid, 25); T.eq(s.chips, 75); T.eq(s.blackjack.hands, 1) end,
begin_refuses_when_broke = function() local s = save.defaults(); s.chips = 10; T.eq(bj.begin(s, "deck"), false); T.eq(s.chips, 10); T.eq(s.blackjack.hands, 0) end,
test_cannot_wager_at_cap = function() local s = save.defaults(); s.chips = 999; s.startLevels.deck = 4; local ok, why = bj.canWager(s, "deck"); T.eq(ok, false); T.eq(why, "cap") end,
test_double_needs_chips = function() local s = save.defaults(); s.chips = 30; local _, paid = bj.begin(s, "deck"); local h = rules.deal(deckFrom({ 5, 9, 6, 7, 10 })); T.eq(bj.canDouble(s, h, paid), false) end,
win_adds_level = function() local s = save.defaults(); T.eq(bj.settle(s, "deck", "win", 25), 1); T.eq(s.startLevels.deck, 2) end,
test_natural_clamps_to_cap = function() local s = save.defaults(); s.startLevels.deck = 3; T.eq(bj.settle(s, "deck", "natural", 25), 1); T.eq(s.startLevels.deck, 4) end,
pity_after_three_losses = function() local s = save.defaults(); for i = 1, 3 do bj.settle(s, "deck", "lose", 25) end; T.eq(bj.settle(s, "deck", "win", 25), 2); T.eq(s.blackjack.lossStreak, 0) end,
push_refunds = function() local s = save.defaults(); local _, refund = bj.settle(s, "deck", "push", 50); T.eq(refund, 50); T.eq(s.chips, 50) end,
surrender_refunds_half_and_counts_as_loss = function() local s = save.defaults(); local _, r = bj.settle(s, "deck", "surrender", 25); T.eq(r, 12); T.eq(s.blackjack.lossStreak, 1) end,
old_save_gets_blackjack_defaults = function() local fs = memFs({ ["save.lua"] = "return {chips = 5}" }); local d = save.load(fs); T.eq(d.startLevels.deck, 1); T.eq(d.blackjack.hands, 0) end,
```
(`settle` adds any refund to `save.chips`.)
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Commit** — `feat: blackjack stakes, settlement, and weapon start levels`

---

### Task 7: Blackjack scene

**Files:** Create `src/scenes/blackjack.lua`; modify `main.lua` (register), `data/sprites.lua` (suits); verify by screenshots

**Interfaces:**
- Consumes: `rules.*`, `table.*`, `menu_list`, `grace`, `chip_counter`, `loadout`-style icon for the wagered weapon.
- Sprites: `suit_h`, `suit_d` (red `R`), `suit_s`, `suit_c` (`k`), 5×5 each. Cards are drawn in code: 28×40 white `w` rounded rect with a `k` border, rank text (A, 2–10, J, Q, K) top-left and the suit sprite center; the hidden card is a red `r` back with a `y` diamond pattern.

Layout and behavior:
- Red felt table (`r`/`d`) filling the left two thirds; dealer cards on top, player cards below, each hand's total next to it (dealer shows only the up card's value until revealed). Big result text after a hand: WIN (+1 LEVEL), BLACKJACK! (+2 LEVELS), PUSH, BUST, LOSE, SURRENDERED; pity shown as "Lucky streak: next win +2" when `lossStreak >= 3`.
- Right panel: wagered weapon icon + "Deck of Cards — starts at Lv N (max 4)", "Stake: S chips", and a `menu_list` whose items depend on the phase:
  - between hands: **Deal** (disabled with hint "Need S chips" or "Max level") and **Back** (→ casino).
  - during a hand: **Hit**, **Stand**, **Double** (disabled unless `table.canDouble`), **Surrender** (disabled unless `rules.canSurrender`). Back/Esc does nothing mid-hand.
- The dealer's cards are revealed one at a time, 0.35 s apart, after the player stands. Settlement and save happen once, when the hand reaches `"done"`. Win/natural: the weapon icon pops and the gambler's level text flashes gold.
- 0.3 s input grace on entering the scene and after each Deal (Review Focus: double-taps).
- `blackjack:quit()` → `rules.autoFinish`, settle, save (Review Focus 3).

- [ ] **Step 1: Implement.**
- [ ] **Step 2: Verify by screenshot** (dev save, F3 for chips): between hands; mid-hand with Double enabled; a resolved hand. Play several hands with `--keys` and confirm the save's `startLevels.deck` and `blackjack.hands` change as expected; quit mid-hand and confirm the hand was settled.
- [ ] **Step 3: Run tests — PASS.**  - [ ] **Step 4: Commit** — `feat: blackjack table`

---

### Task 8: Casino room and menu wiring

**Files:** Create `src/scenes/casino.lua`; modify `src/scenes/menu.lua`, `src/scenes/plinko.lua`, `src/scenes/blackjack.lua`, `main.lua`, `data/sprites.lua`

**Interfaces:**
- Main menu: **Start Run**, **Casino**, **Stats**, **Quit**. Plinko and blackjack Back/Esc → `"casino"`. Casino Back/Esc → `"menu"`.
- Sprites: `plinko_cabinet` (20×28 map at scale 2 → 40×56: gold `y` frame, `k` glass with `y` peg dots, `r` base), `bj_table` (32×16 at scale 2 → 64×32: half-round `r` felt with `N`/`n` wood rim, three `w` card specks), `devil` (16×16 at scale 2: `R` horned silhouette, `y` eyes, `k` shadow), `candle` (4×10: `w` wax, `o`/`y` flame), `carpet` (16×16: `c`/`C` diamond pattern with `y` dots).
- `casino.hotspots` (data in the scene): `{ id = "plinko", x, y, w, h, scene = "plinko", title = "PLINKO", desc = "Drop balls for permanent stat upgrades." }`, `{ id = "blackjack", ..., title = "BLACKJACK", desc = "Bet chips to make a weapon start runs higher." }`.

Behavior:
- Room: back wall (top 40%) dark red `d` with `y` wainscot line and two candle sconces whose flames flicker (alpha and 1-px height jitter); a high-roller window at top center where the devil idles (2-px bob, eyes blink every few seconds); carpet floor below; drifting embers (reuse backdrop's ember code).
- Plinko cabinet on the left, blackjack table on the right. The selected hotspot gets a pulsing `y` outline and its title + description in a panel at the bottom.
- The gambler stands in front of the selected table and tweens there (0.25 s ease-out) when the selection changes, facing it.
- Left/Right (and Up/Down) change the selection; Confirm enters; mouse hover selects, click enters; a **Back** button bottom-left and Esc return to the menu. 0.2 s input grace on enter. Chip counter top-right.

- [ ] **Step 1: Implement.**
- [ ] **Step 2: Verify by screenshot** — casino with each table selected; menu → Casino → Plinko → Back lands in the casino; Casino → Blackjack → Back lands in the casino; Casino → Back lands on the menu.
- [ ] **Step 3: Run tests — PASS.**  - [ ] **Step 4: Commit** — `feat: illustrated casino room`

---

### Task 9: Full-loop check, README, push

- [ ] **Step 1:** Dev-save loop by screenshots: run to 3:00+ with F2/F4 (tiers and bullets present), run end banks a mixed-denomination haul, Casino → Blackjack win raises `startLevels.deck`, next run starts at that level (HUD shows it).
- [ ] **Step 2:** README: controls for the casino and blackjack; note tier numbers live in `data/enemies.lua` and blackjack numbers in `data/blackjack.lua`.
- [ ] **Step 3:** `luajit tests/run.lua` — all PASS.
- [ ] **Step 4:** Commit and push the branch.
