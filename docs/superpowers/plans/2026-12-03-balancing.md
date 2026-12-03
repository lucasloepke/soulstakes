# Balancing Pass Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A repeatable benchmark report from a headless simulator, then the level 1 run and the casino tuned until the report passes.

**Architecture:** `tools/balance/` holds a simulator that plays runs through the game's own modules (`sim.lua`), two bots (`bots.lua`), multi-attempt campaigns with casino spending (`campaign.lua`), and the benchmark targets and report (`benchmarks.lua`, `report.lua`). Tuning then changes data files one lever at a time, logged with each report's delta.

**Tech Stack:** LuaJIT, the project's headless test runner (`luajit tests/run.lua`).

**Spec:** `docs/superpowers/specs/2026-12-03-balancing-design.md`

## Global Constraints

- Report: `luajit tools/balance/report.lua` (all seeds) or `--quick`; prints a table and PASS/FAIL per benchmark; exits non-zero on any FAIL.
- Seeds fixed; 20 per configuration (quick: 6).
- A loss is a death, or a boss fight still going after 240 s.
- Chests open on timers at 105 s and 195 s. Vaults use the game's own schedule (`src/game/vaults.lua`) and data.
- Bots are fixed before tuning (Task 5). A later bot change is a logged decision with reports before and after.
- Blackjack cap: Lv 3.
- Tuning order: vaults → vault bursts → XP curve → weapon parity → boss → casino → spawn curve (last resort). One lever at a time, each logged in `docs/superpowers/backlog/balancing.md` under "Tuning log" with the report delta.

## Review Focus

1. A sim run that never ends (bot stuck, boss never dies): must stop at the 240 s boss timeout or 300 + 240 s total.
2. The sim mutating shared module state between runs (pooled tables, `package.loaded` caches, `spawner.kindStats` cache after a data change): two runs with the same seed must give the same result.
3. A campaign whose save has no chips, or a weapon already at the blackjack cap: spending does nothing and doesn't loop.
4. A benchmark whose sample is empty (no run reached the boss): the report shows FAIL with "no data", not a crash or a pass.
5. Data changes breaking existing unit tests pinned to old numbers (vault surge, blackjack cap): update those tests in the same task as the change.

---

### Task 1: The simulator core

**Files:**
- Create: `tools/balance/sim.lua` (replaces the investigation script; `tools/balance/batch.lua` is deleted)
- Test: `tests/test_balance_sim.lua`

**Interfaces:**
- Produces: `sim.run(opt) -> T`. `opt = { weapon = "deck", seed = 1, bot = <bot from bots.new>, save = { upgrades = {}, relics = {}, startLevels = {} }, maxTime = nil }`. `maxTime` stops the run early (smoke tests). `T = { result = "won"|"died"|"timeout"|"cut", t, reachedBoss = bool, bossTime, maxedAt|nil, evolvedAt|nil, peakAlive (before 300 s), picks, fallbackPicks, haul, kills }`.
- A run without `opt.bot` uses `bots.new("strong", weapon, rng)` (Task 2); until Task 2 exists, the investigation sim's kiting logic stays inline.
- Vaults: `src/game/vaults.lua` state driven by the sim; the surge multiplies `spawner.rate`; on "opened" the burst (`data/arena.lua` vaults.burst) is dropped as chips at the vault.
- The boss fight: as `run:startBoss`; `result = "timeout"` 240 s after it starts.

- [ ] **Step 1: Write the failing tests:** `every_weapon_survives_thirty_seconds` (for each of deck, dice, coin, aura: `sim.run{weapon=w, seed=3, maxTime=30}.result == "cut"`); `same_seed_same_run` (two runs, seed 5, maxTime 90: equal `kills`, `haul`, `picks`); `the_boss_fight_times_out` (a run with `opt.bossHp = 1e9` and `opt.startAt = 300` ends with `result == "timeout"` at `t` about 540).
- [ ] **Step 2:** `luajit tests/run.lua balance_sim` — Expected: FAIL (module missing).
- [ ] **Step 3: Implement** from the investigation sim; add `opt.startAt` (skip to that time: sets `T.t`, used only by tests) and `opt.bossHp`.
- [ ] **Step 4:** `luajit tests/run.lua` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(balance): headless run simulator`.

### Task 2: The two bots

**Files:**
- Create: `tools/balance/bots.lua`
- Modify: `tools/balance/sim.lua` (steering, card choice and vault decisions come from the bot)
- Test: `tests/test_balance_bots.lua`

**Interfaces:**
- Produces: `bots.new(kind, weaponId, rng) -> bot`, kind `"strong"|"typical"`.
- `bot:steer(w) -> dx, dy` (unnormalised) where `w = { p, enemies = list, bullets = list, chips = list, vault = v|nil, t, aura = bool, ringR }`. Typical sees only things within 320×180 of the player and keeps its last direction for 0.2 s between re-plans.
- `bot:choose(cards, p) -> card`: strong takes the weapon card, then the partner passive, then passives in the order `house_edge, sleight_of_hand, weighted_felt, bouncers_vest, lucky_streak, comp_drinks, soft_shoes, loaded_pockets`, then the heal fallback if below 60% HP, else Big Fortune. Typical does the same 70% of the time, else a random card.
- `bot:wantsVault(spawnTime) -> bool`: strong always; typical only when the vault appeared before 180 s.
- Bullet dodge weight: strong 1, typical 0.4. Aura: both back away only from enemies inside half the ring radius.

- [ ] **Step 1: Write the failing tests:** `strong_takes_the_weapon_card`; `typical_sometimes_picks_at_random` (with `constRng(0.1)` it takes the random branch: returns `cards[1]`); `typical_skips_late_vaults` (`wantsVault(200) == false`, `wantsVault(120) == true`; strong true for both); `typical_only_sees_the_screen` (an enemy at 400 px adds nothing to its steer); `aura_bot_holds_ground` (an enemy at 0.8 × ringR gives a zero steer from enemies).
- [ ] **Step 2:** `luajit tests/run.lua balance_bots` — Expected: FAIL.
- [ ] **Step 3: Implement**; the sim walks the bot into a wanted vault's ring and keeps it inside (steer clamped to the ring) until it opens.
- [ ] **Step 4:** `luajit tests/run.lua` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(balance): strong and typical bots`.

### Task 3: Campaigns and casino spending; blackjack cap Lv 3

**Files:**
- Create: `tools/balance/campaign.lua`
- Modify: `data/blackjack.lua` (`levelCap = 3`), and the blackjack tests pinned to 4
- Test: `tests/test_balance_campaign.lua`

**Interfaces:**
- Produces: `campaign.newSave() -> save` (the fields `src/save.lua` defaults give: chips 0, upgrades, relics, startLevels, blackjack, ballsBought).
- `campaign.bank(save, T)`: adds `economy.bank(T.haul, T.result == "won", balance.deathKeep, false)`.
- `campaign.spend(save, weaponId, rng)`: blackjack hands on `weaponId` (via `src/blackjack/table.lua` and `rules.lua`, basic strategy: double on 10–11 when allowed, hit below 17) until `bj.canWager` is false, then plinko balls (`src/plinko/board.lua`: `tryBuy`, drop at a random x in `dropMin..dropMax`, `settle`, `award`) until a ball can't be bought.
- `campaign.run({ weapon, seed, bot = "typical", attempts = 3 }) -> { runs = {T...}, wonBy = n|nil }`: stops after the first win.

- [ ] **Step 1: Write the failing tests:** `spending_nothing_with_no_chips` (save unchanged, terminates); `blackjack_stops_at_the_cap` (startLevels.deck = 3, chips 10000: no blackjack hand is played); `plinko_spends_down_the_chips` (chips 500 → chips < next price, `ballsBought > 0`, some upgrade > 0); `a_death_banks_half` (haul 1000 died → +500); `cap_is_three` (`require("data.blackjack").levelCap == 3`).
- [ ] **Step 2:** `luajit tests/run.lua balance_campaign` — Expected: FAIL.
- [ ] **Step 3: Implement**; update existing blackjack tests that assumed cap 4.
- [ ] **Step 4:** `luajit tests/run.lua` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(balance): campaigns with casino spending; blackjack caps at Lv 3`.

### Task 4: Benchmarks and the report

**Files:**
- Create: `tools/balance/benchmarks.lua`, `tools/balance/report.lua`
- Test: `tests/test_balance_report.lua`

**Interfaces:**
- `benchmarks` is a list of `{ id = "B1", name, check = function(results) -> pass(bool), shown(string) }`, B1–B6 as the spec's table (B7 is the unit test from Task 3).
- `report.collect(seeds) -> results`: `results.strong[weapon] = {T...}` for all four weapons (attempt 1, fresh save) and `results.campaigns = {...}` (typical, Deck).
- `report.evaluate(results) -> rows` (`{ id, name, pass, shown }`); an empty sample is `pass = false, shown = "no data"`.
- CLI: `luajit tools/balance/report.lua [--quick]` prints a per-weapon table (win, reach boss, median death, maxed, evolved, peak, fallback, haul) and the benchmark rows; `os.exit(1)` on any FAIL.

- [ ] **Step 1: Write the failing tests:** `b1_passes_inside_the_band` (fabricated 20 runs, 5 won, 12 reached boss → PASS); `b1_fails_outside` (0 won → FAIL); `empty_sample_is_no_data` (`results.strong.deck = {}` → B1 FAIL, shown "no data").
- [ ] **Step 2:** `luajit tests/run.lua balance_report` — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `luajit tests/run.lua` — Expected: PASS. Then `luajit tools/balance/report.lua --quick` runs end to end.
- [ ] **Step 5: Commit** `feat(balance): benchmarks and the report`.

### Task 5: Baseline

- [ ] **Step 1:** `luajit tools/balance/report.lua > baseline.txt` (full seeds; not committed). Copy the table and benchmark rows into `docs/superpowers/backlog/balancing.md` under "## Tuning log" as "Baseline".
- [ ] **Step 2: Commit** `docs: balancing baseline report`.

### Task 6: Tune

One lever at a time, in the Global Constraints order, each with a quick report while exploring and a full report before its log entry. Each entry: the change (file and numbers), the full report's benchmark rows, and one line on why.

- [ ] **Step 1: Vaults** (`data/arena.lua` vaults: `surge`, `life`, `lastBy`). Starting point 1.6, 40, 170. Update `tests/` vault tests pinned to old values.
- [ ] **Step 2: Vault bursts** (`vaults.burst`). Starting point `{ blue = 3, green = 8 }`.
- [ ] **Step 3: XP curve** (`data/balance.lua` luck) only if B4/B5 fail.
- [ ] **Step 4: Weapon parity** (`data/weapons.lua`). Deck up, Coin down, others per B3.
- [ ] **Step 5: Boss** (`data/enemies.lua` boss hp; `data/boss.lua` patterns if a fight runs past about 90 s for a winning strong Deck).
- [ ] **Step 6: Casino** (`data/plinko.lua` growth and buckets) per B2.
- [ ] **Step 7: Spawn curve** (`data/enemies.lua` spawn) only if B1 or B6 still fail.
- [ ] After each step: `luajit tests/run.lua` PASS; commit `tune(balance): <lever>` with the log entry.

### Task 7: Final

- [ ] **Step 1:** `luajit tests/run.lua` and `luajit tools/balance/report.lua` — Expected: all PASS (any benchmark left failing gets a ledger ruling and a line in the PR).
- [ ] **Step 2:** Play-check screenshots: a run at 3:30 with a vault up (`--scene run --stress` as needed), and the boss fight; look at each.
- [ ] **Step 3:** Roadmap: balancing pass to Done.
- [ ] **Step 4:** Commit `docs: balancing pass done`, push, open a PR against `feature/6c-evolutions` (or `main` once PR #14 has merged), call `mcp__ccd_pr__get_status`.
