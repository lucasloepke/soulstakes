# Level Select and Menu Backdrop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The circle pick shows relics and trophies instead of bosses, under "LEVEL SELECT", and the shared backdrop
becomes the main menu's dark hellfire.

**Architecture:** A pure `pick.card(save, i)` gives each card's content (testable, boss-free); `draw` renders it.
`backdrop.draw(t)` keeps its signature and drives the shared hellfire from `t`'s change via a pure `backdrop.step`.

**Tech Stack:** Lua (LuaJIT), Love2D; tests `luajit tests/run.lua [filter]`; screenshots via `--scene X --shot`.

**Spec:** `docs/superpowers/specs/2026-12-06-level-select-design.md`

## Global Constraints

- No boss sprite or boss name on the pick screen; no sin line.
- Title copy: "LEVEL SELECT".
- Every `backdrop.draw(t)` call site stays unchanged (circle pick, weapon pick, run end, options, statistics,
  blackjack, plinko, slots).

## Review Focus

1. A circle with 0 wins → trophy dimmed with "× 0", relic a shadow, no check (Task 1 test
   `an_unwon_circle_shows_a_dim_trophy_and_a_shadow_relic`).
2. The backdrop's first draw (no previous `t`) and a jump between screens (big `t` change) → dt 0 and dt capped at
   0.1 (Task 2 test `the_backdrop_steps_the_fire_gently`).
3. A screen whose `t` restarts at 0 (a new scene) → dt never negative (same test).
4. Eight screens over the new backdrop → the tables, cards and text stay readable (Task 2 screenshot step).
5. The hellfire shared with the main menu → returning to the menu doesn't reset or double-speed it (Task 2: one
   `update` per backdrop draw, from `t`'s change only).

---

### Task 1: Trophy sprite and the pick cards

**Files:** Modify `data/sprites.lua` (new `trophy`, 12×12), `src/scenes/pick_circle.lua`; Test `tests/test_circles.lua`

**Interfaces:**
- Produces: `pick.card(save, i) -> { label = "CIRCLE i", name, relicIcon, relicName, held: boolean, wins: integer }`

- [ ] **Step 1: Write the failing tests**

```lua
  the_level_select_card_shows_the_relic_not_the_boss = function()
    local pick = require("src.scenes.pick_circle")
    local s = save.defaults(); s.circle.wins[1] = 3; s.bossRelics.keyring = true
    local c = pick.card(s, 1)
    T.eq(c.label, "CIRCLE 1"); T.eq(c.name, "THE PIT"); T.eq(c.relicIcon, "relic_keyring")
    T.eq(c.relicName, "Pit Boss's Keyring"); T.eq(c.held, true); T.eq(c.wins, 3)
    T.eq(c.boss, nil); T.eq(c.bossName, nil); T.eq(c.sin, nil)
  end,
  an_unwon_circle_shows_a_dim_trophy_and_a_shadow_relic = function()
    local c = require("src.scenes.pick_circle").card(save.defaults(), 2)
    T.eq(c.held, false); T.eq(c.wins, 0); T.eq(c.relicName, "Lady Luck's Favor")
  end,
  there_is_a_trophy_sprite = function() T.ok(require("data.sprites").trophy) end,
```

- [ ] **Step 2: Run** `luajit tests/run.lua circles` — expected: the three FAIL (`card` nil, no trophy).
- [ ] **Step 3: Implement** `pick.card` and the 12×12 gold `trophy` map (palette `y`/`o`/`k`/`n`); redraw the card:
  label small, name, relic icon at 2× in the middle (lit + a check when held, shadowed when not) with its name,
  trophy + "× N" near the bottom (dimmed at 0). Title "LEVEL SELECT". Drop the `bosses`/`enemies` requires.
- [ ] **Step 4: Run** `luajit tests/run.lua` — expected: all pass (the sprite tests check the new map's palette and shape).
- [ ] **Step 5: Commit** `feat(9): level select shows each circle's relic and your trophies, not the boss`

### Task 2: The hellfire backdrop

**Files:** Modify `src/ui/backdrop.lua`; Test `tests/test_hellfire.lua`

**Interfaces:**
- Produces: `backdrop.step(t) -> dt` (pure; remembers the last `t`): 0 on the first call, `t - last` clamped to
  [0, 0.1] after.

- [ ] **Step 1: Write the failing test** `the_backdrop_steps_the_fire_gently`: after `backdrop.reset()`,
  `step(5) == 0`; `step(5.016)` ≈ 0.016; `step(9) == 0.1`; `step(0) == 0`.
- [ ] **Step 2: Run** `luajit tests/run.lua hellfire` — expected: FAIL (`step` nil).
- [ ] **Step 3: Implement** `backdrop.step`/`reset`; `draw(t)`: fill palette `k`, `hellfire.ensureLit()`,
  `hellfire.update(backdrop.step(t))`, `hellfire.draw(sink, alpha)` lower and dimmer than the menu's (70, 0.75).
- [ ] **Step 4: Run** `luajit tests/run.lua` — expected: all pass.
- [ ] **Step 5: Screenshot** all eight screens (back up and restore the dev save); tune sink/alpha until every table,
  card and line of text reads clearly.
- [ ] **Step 6: Commit** `feat(9): the menu's hellfire replaces the brick behind the menus and tables`
