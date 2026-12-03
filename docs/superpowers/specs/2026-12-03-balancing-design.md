# Balancing pass — benchmarks and tuning

The level 1 run, and the casino between runs, tuned against benchmarks that a headless simulator checks.
Built on step 6c (passives and evolutions). Findings that led here: `docs/superpowers/backlog/balancing.md`.

## Why

- The run feels fine until minute 3–4, then a flood kills you and cuts off your escapes. Even a maxed build
  can't win honestly. The sim pins it on vault surges landing on the busiest minute.
- Vault bursts give so much XP that the weapon maxes by 1:00. The run's building happens in one burst instead of
  across five minutes, and the evolution comes at the first chest instead of the second.
- The boss is barely a test: any ranged weapon that reaches him almost always wins.
- The weapons are far apart (the Coin wins with every vault ignored; the Deck, the starting weapon, is weakest).
- The casino is cheap next to a haul. Blackjack's +3 starting levels cost a few percent of one run.
- The user wants changes checked by automated runs against set numbers, not by hand-playing each one.

## Decided with the user

- **The level 1 boss takes a typical player 2–3 attempts; a strong player can win the first try.**
- **What makes attempt 2–3 win is both skill and the casino.** A strong player wins attempt 1 about a quarter of
  the time. One or two hauls spent in the casino bring a typical player to winning by attempt 3 most of the time.
- **Blackjack gives at most 1–2 starting levels per weapon** (the cap becomes Lv 3).
- Balance is checked by automated runs against benchmarks.

## Approaches

For the checking tool:
- **A headless simulator in the repo that runs the game's own code (picked; my call, the user handed over the
  how).** Enemy, spawner, weapon, chip, deal, chest, stats, bullet, boss-pattern, plinko and blackjack modules
  already run without the window (the tests do). A 5-minute run takes about a second, so a full report of a few
  hundred runs takes a few minutes, and a tuning change acts on the same code the game runs.
- Driving the real game with LÖVE at a raised time scale. Exact, but slow (each run is a process with a window)
  and hard to read results from. Rejected.
- A spreadsheet model of spawn HP against weapon DPS. Instant, but the flood is emergent (crowding, kiting,
  surges), which a sheet can't show. Rejected.

For the tuning:
- **Tune the levers the sim shows cause each problem (picked; my call):** vaults, vault XP, weapon parity, the
  boss, casino prices. Re-run the report after each and keep a log.
- Re-curve everything (spawn rate, HP scaling, every weapon). Bigger blast radius, harder to tell what fixed
  what. Only if the levers above can't meet the benchmarks.

## The tool (`tools/balance/`)

`luajit tools/balance/report.lua` runs the benchmark suite and prints a table, each benchmark PASS or FAIL,
and exits non-zero if any fails. `--quick` uses fewer seeds for a fast look. Seeds are fixed, so a report is
repeatable and two reports differ only by the change made between them.

**One run** (`sim.lua`): the game's own modules, as the 6c investigation sim did. What it leaves out, and why
that's acceptable:
- Breakables, power-ups and potions, roulette mods and cursed machines. All but some roulette curses help the
  player, so the benchmarks read slightly hard; a margin is built into the targets.
- Guardian fights: the lairs open at 1:30 and 3:00; each chest is opened on a timer at 1:45 and 3:15 (my call:
  about 15 s per fight).
- Slots: they spend gold chips, which only a boss win drops, so they don't affect reaching the first win.

**Two bots**, fixed before tuning starts so they can't drift toward passing:
- **Strong**: sees the whole arena, re-plans every frame, sidesteps bullets, opens every vault (walks into the
  ring and stays there, dodging inside it, until it opens), takes the weapon card, then its partner passive, then
  passives in a fixed order.
- **Typical**: sees only about a screen around it (the real view, 640×360 at 1×), re-plans every 0.2 s,
  dodges bullets less, opens a vault only when it appears before 3:00, and takes a random card 30% of the time.
- With the aura, both bots hold ground instead of kiting (they back away only from what is inside half the
  ring's radius), since the aura needs enemies close.

**A campaign** (`campaign.lua`): attempt 1 on a fresh save; the run's haul is banked as the game banks it (a
win keeps all, a death keeps half, no double or nothing); between attempts the haul is spent the way a typical
player would (my call): blackjack on the starting weapon until capped, playing basic strategy (hit below 17, double on
10 and 11), then plinko drops with the rest, landing through the real plinko board. Then the next attempt runs with
the save's upgrades and starting level.

**A loss** is a death, or a boss fight still going after 4 minutes (my call: nobody plays a fight that long).

**What it measures** per configuration: win rate, the rate of reaching the boss, median time of death, median
time the weapon maxes, median evolution time, peak enemies alive, fallback picks, haul.

**A smoke test** in `tests/` runs 30 simulated seconds with each weapon, so the tool keeps working as the
game changes.

## Benchmarks (`tools/balance/benchmarks.lua`)

| # | Benchmark | Target |
| --- | --- | --- |
| B1 | Strong bot, attempt 1, Deck at Lv 1, no upgrades | beats the boss in 15–40% of runs; reaches him in 40–80% |
| B2 | Typical bot, Deck campaigns | wins attempt 1 in at most 15%; has won by attempt 3 in 60–85% |
| B3 | Weapon parity: strong bot, attempt 1, each weapon | each win rate within 20 points of the Deck's |
| B4 | Pacing: strong bot, Deck | weapon maxes at a median 1:45–2:45; evolves at the second chest (median at least 3:00) |
| B5 | Filler: strong bot | at most 3 fallback picks per run (median) |
| B6 | The flood: strong bot, before 5:00 | median peak alive at most 160 |
| B7 | Blackjack | a weapon starts at Lv 3 at most (unit test) |

## Tuning (direction, with starting points; the final numbers come from the report)

Order: record the baseline report, then change one lever at a time, re-running the report after each. Each
change goes in a tuning log (in `docs/superpowers/backlog/balancing.md`) with its report delta.

1. **Vaults** (B6, B1). Surge 2.5× → about 1.6×, life 60 s → about 40 s, the last vault by about 2:50 instead of
   3:40, so no surge lands on minute 4.
2. **Vault bursts** (B4). About two level-ups' worth of XP instead of seven (red 3, blue 10, green 16 → about
   blue 3, green 8). They stay worth the risk through chips (haul), not levels.
3. **XP curve** (B4, B5) if 1–2 don't land the pacing: the luck curve's per-pick step.
4. **Weapon parity** (B3). The Deck up (damage or cooldown), the Coin down (damage, bounce range or bounces),
   the others as the report says.
5. **The boss** (B1). Health up from 2500 until a strong attempt-1 Deck wins 15–40%. If health alone makes it a
   damage sponge (a fight past about 90 s), raise the pattern pressure instead.
6. **Casino** (B2, B7). Blackjack's cap Lv 4 → Lv 3 (decided). Plinko's growth and bucket amounts as B2 needs.
7. **Spawn curve** only if 1–6 can't meet B1 and B6.

## Goals, non-goals, anti-goals

- Goals: the benchmarks pass; the report is one command and is repeatable; the tuning log says what changed and
  why.
- Non-goals: new content; slots, relics and roulette wedges (they don't block the first win); the aura's
  design (it gets a fair bot, not a rework); levels beyond level 1.
- Anti-goals: changing a bot to make a benchmark pass (a bot change is its own logged decision, with the report
  before and after); difficulty from tankier enemies alone (spongy fights); an attempt 1 a strong player can't
  win; a casino purchase that decides the run on its own.

## Left to the builder

- The bot code, within the behaviours above; the report's layout.
- The final numbers for every lever, as the report and the tuning log justify them.
- Seeds per configuration (enough that a benchmark doesn't flip between reports on noise; 20 is the starting
  point).
