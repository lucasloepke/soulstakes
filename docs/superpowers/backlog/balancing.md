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

## Measured after 6c (headless sim, 2026-12-03)

A throwaway simulator, `tools/balance/sim.lua` (not committed yet), plays a run with the game's own enemy,
spawner, weapon, chip, deal, chest, bullet and boss-pattern code. A bot kites away from enemies, sidesteps
bullets, circles the arena and picks up chips when it's safe. It levels the weapon first, then the partner
passive, then House Edge, Sleight of Hand and so on. It doesn't model guardians (the two chests come at 1:45
and 3:15), breakables, power-ups, roulette mods or cursed machines. It sees the whole arena at once, and it
plays the aura badly (it kites, where the aura wants you close). About 0.7 s per run;
`luajit tools/balance/batch.lua "{vaults='ignore'}" 8` prints medians over 8 seeds.

Wins are out of 8 runs; "dies" is the median time of death.

| First attempt, no casino upgrades | Deck | Dice | Coin | Aura |
| --- | --- | --- | --- | --- |
| No vaults | 3/8, dies 4:21 | 8/8 | 8/8 | 0/8 |
| Vaults ignored (each surge lasts 60 s) | 0/8, dies 4:07 | 0/8 | 8/8 | — |
| Vaults opened, surge 25 s | 5/8 | 7/8 | — | — |
| Vaults opened, surge 40 s | 2/8 | 6/8 | — | — |
| Vaults opened, surge 12 s (best case) | 6/8 | 8/8 | 8/8 | — |

Findings:

1. **The flood is the vaults.** A vault's surge multiplies spawns by 2.5 until it's opened (8 s standing in
   its ring) or fades (60 s). The schedule puts the last vault at about 3:40, when the base rate is already 3.4–4.2
   a second, so an unopened late vault means 8.5–10 spawns a second for a minute. Opening it means standing
   still in the middle of that. Ignoring vaults takes the Deck from 3/8 to 0/8 and the Dice from 8/8 to 0/8.
2. **Vault bursts are an XP firehose.** Each burst is worth 144 XP (3 red, 10 blue and 16 green chips). Maxing
   a weapon takes 119 XP, so whoever opens the first vault (about 1:00) has a maxed weapon at 1:00 and evolves
   at the first chest (1:45), not around 3:00 as 6c planned. It's also about 630 chips of haul per vault.
3. **The boss isn't the wall; the swarm is.** Whenever a ranged weapon reached the boss, it almost always killed
   him (the Deck sometimes dies in the fight). Today an attempt fails at minute 3–4, before the boss. The
   2–3-attempt target needs the swarm made more readable and the boss made the real test.
4. **The weapons are far apart.** With no vaults, the Coin peaks at 37 enemies alive against 119 for the Deck,
   and it wins even with every vault ignored. The Deck is the weakest ranged weapon, and it's the one everyone
   starts with. The aura can't be judged with this bot. Kiting it, the bot reaches the boss but can't kill him
   in 4 minutes.
5. **6c fixed the endless levelling.** About 25 real picks a run and about 2 fallback picks (before 6c, every
   pick after the 12th was filler).
6. **The gambling prices don't scale with the haul.** One run's haul (3,000–6,000 with vaults opened; a death
   keeps half) buys about 22 plinko drops or about 17 blackjack hands. Blackjack Lv 1→4 takes about 5–6 hands at
   25–60 chips: a few percent of one haul. Plinko is the bigger lever. About 22 drops, mostly from the middle
   buckets, is roughly +100 HP, +27% damage, +12% fire rate and +12% speed. With that, an attempt-2 Dice wins
   8/8 even with vaults ignored, but the Deck still only wins 2/8.

Candidate benchmarks for the balancing spec (to agree with the user):
- First attempt (Deck Lv 1, no upgrades, vaults played normally): reaches the boss in about half the runs and
  beats him in about 20–35%.
- Attempts 2–3 (after one or two hauls spent in the casino): wins in about 60–80%.
- No ranged weapon wins more than about 1.5× as often as another; the aura gets its own bot (orbit close).
- The weapon maxes around 2:00–2:30 and evolves at the second chest, as 6c planned.
- At most a few fallback picks a run.
- Blackjack Lv 4 on one weapon costs about one first-run haul, or the cap drops to Lv 2–3.

## Tuning log

Reports from `luajit tools/balance/report.lua` (20 seeds per configuration). One lever per entry.

### Baseline (6c as merged, blackjack cap Lv 3)

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck      0%     0%    4:06    2:11    3:15   187    0    951
dice     25%    25%    4:04    1:38    3:15    96    0   1814
coin     95%    95%    4:32    1:11    1:45    46    0   4761
aura      0%    15%    4:01    2:09    3:15   312    0    712
typical Deck campaigns (20): won by attempt 1 0%, 2 0%, 3 5%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 0%, reaches 0%
B2   FAIL Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 0%, by 3 5%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 0%; dice 25%, coin 95%, aura 0%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 2:11, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 312
```

Strong Deck runs die at 4:03–4:21 in 19 of 20 seeds. A trace of seed 1: the vault at 3:40 brings a 2.5x surge, alive goes 70 → 168 in 30 s, and the bot loses 68 HP in ten seconds inside the ring.

### 1. Vaults: surge 2.5 → 1.6, life 60 → 40 s, last by 3:40 → 2:50 (`data/arena.lua`)

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     45%    50%    4:24    1:56    3:15   108    0   2973
dice     80%    80%    3:58    1:18    1:45    86    0   4074
coin    100%   100%       -    1:11    1:45    34    0   5547
aura      0%    35%    4:07    2:12    3:15   295    0    722
typical Deck campaigns (20): won by attempt 1 0%, 2 30%, 3 65%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 45%, reaches 50%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 0%, by 3 65%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 45%; dice 80%, coin 100%, aura 0%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 295.5
```

No surge lands on minute 4 any more. Strong Deck 0% → 45% wins, campaigns by attempt 3 5% → 65%. Reaching the boss now nearly always means beating him (45 of 50): the boss is the next problem, after weapon parity.

### 2. Vault bursts: tried `{ blue = 3, green = 8 }`, rejected (kept `{ red = 3, blue = 10, green = 16 }`)

Quick report with the smaller burst: strong Deck 45% → 0% wins (maxes 2:31), campaigns by attempt 3 → 33%. With the vault surge fixed, the Deck already maxes at a median 1:56 (B4 passes), so the burst is no longer front-loading the run. It is now what carries the Deck to minute 5. Step 3 (XP curve) is skipped for the same reason: B4 and B5 pass.

### Tool fix: reports repeat across processes

The same seed gave a different run in a new process. The sim's `pairs()` over the vault burst could draw the rng in a different order depending on what else the process had done, so it now goes in a fixed order (the JIT turned out to be a second cause; see the later tool fix). Earlier reports in this log (baseline, step 1) are single draws of that noise. The burst now drops in a fixed colour order, and `same_seed_same_run_in_another_process` checks four processes agree. Step 1 re-run, deterministic (aura bot unchanged):

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     25%    30%    4:25    1:56    3:15   114    0   1283
dice     90%    90%    4:18    1:18    1:45    85    0   4554
coin    100%   100%       -    1:11    1:45    36    0   5057
aura      0%    35%    4:12    2:12    3:15   218    0    749
typical Deck campaigns (20): won by attempt 1 0%, 2 25%, 3 70%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 25%, reaches 30%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 0%, by 3 70%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 25%; dice 90%, coin 100%, aura 0%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 218
```

### Bot change: the aura closes on the boss

The aura bot held ground the whole run, so in the boss fight it circled out of reach and never got him into the ring (Lv 1 aura from 5:00: about 100 damage in four minutes, every fight a timeout). An aura player walks onto the boss. In the boss fight both bots with the aura now keep him at about 0.7 of the ring radius, still dodging bullets. Other weapons are unchanged. After:

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     25%    30%    4:25    1:56    3:15   114    0   1283
dice     90%    90%    4:18    1:18    1:45    85    0   4554
coin    100%   100%       -    1:11    1:45    36    0   5057
aura     15%    35%    3:30    2:12    3:15   218    0    699
typical Deck campaigns (20): won by attempt 1 0%, 2 25%, 3 70%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 25%, reaches 30%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 0%, by 3 70%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 25%; dice 90%, coin 100%, aura 15%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 218
```

### 4. Weapon parity (`data/weapons.lua`)

- Deck: the Stacked Deck also gets `mult = { damage = 2, cooldown = 0.7 }`. Its ring of 12 puts one card on a single target, where the aimed fan put two or three, so evolving cut its boss damage. Boss fights ran 161–195 s.
- Dice: damage 6 → 4.5.
- Coin: damage 14 → 8; Double Eagle flips half its hits instead of all of them.
- Aura: damage 8 → 11.

These were chosen together with the boss (step 5), since parity is measured in wins and the boss decides wins once a weapon survives. Against today's boss:

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     80%    80%    4:19    1:56    3:15    91    0   3871
dice     50%    50%    4:19    1:37    3:15   108    0   1987
coin    100%   100%       -    1:12    1:45    54    0   5544
aura     30%    65%    5:00    1:23    3:15   213    0   2049
typical Deck campaigns (20): won by attempt 1 15%, 2 65%, 3 85%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 80%, reaches 80%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 15%, by 3 85%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 80%; dice 50%, coin 100%, aura 30%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 213
```

The Coin still reaches the boss in every run: even at damage 8 it clears the swarm (peak 54 alive). Its parity comes from the boss fight, where it is now the slowest killer.

### 5. Boss patterns (`data/boss.lua`): ring every 3.2 → 2.0 s, 14 → 22 bullets, speed 85 → 130; fan every 1.9 → 1.3 s, 5 → 8 bullets, speed 140 → 190; spiral from 50% → 60% health

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     30%    80%    5:19    1:56    3:15    91    0   3518
dice     35%    50%    4:30    1:37    3:15   108    0   1987
coin     45%   100%    6:01    1:12    1:45    54    0   4599
aura      0%    65%    5:10    1:23    3:15   213    0   1991
typical Deck campaigns (20): won by attempt 1 0%, 2 50%, 3 85%

B1   PASS Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 30%, reaches 80%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 0%, by 3 85%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 30%; dice 35%, coin 45%, aura 0%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 213
```

Health was tried first, per the spec. At 3500 HP no ranged weapon lost more often, and Deck fights ran past 90 s. The strong bot took under one hit per fight from the old patterns, so the fight was only a matter of time; 3200 HP plus faster patterns moved nothing either. Boss health stays 2500. Pattern pressure was swept at three levels (Deck wins 70% / 50% / 15%), and this is the level between the last two. Fights now kill: deaths at 5:08–6:17.

The Aura fails B3 and B6. At melee range the aimed fan covers the player, so each volley lands (12 damage every 1.3 s): an Aura at max level dies about 14 s into the fight, whatever its numbers (damage 14, a bigger ring, faster hits and heal-on-hit were all tried: 0% wins). Standing at the ring's edge instead did no better. Any bullet pattern is densest near the boss, so a melee weapon needs a design answer (an Aura rework, or a boss pattern that leaves room up close), which this pass leaves out (spec non-goal: the aura's design).

### 6. Casino: plinko HP buckets +10 → +6 HP (`data/plinko.lua`); campaigns measured over 40 seeds

Blackjack's cap went to Lv 3 with the tool (B7). With the boss fixed, typical campaigns sat at the top of B2 (85% won by attempt 3, 20 seeds), and 20-seed draws swung about 10 points. The report now runs 40 campaigns. Price growth 1.25 / 1.3 / 1.35 gave 90% / 82% / 75%, not in order, and a steep curve would price plinko out of the levels after this one. The two +10 HP buckets are where most balls land, and +6 HP brings the campaign to the middle of the band:

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     30%    80%    5:17    1:56    3:15    91    0   3284
dice     35%    50%    4:30    1:37    3:15   108    0   1987
coin     45%   100%    6:01    1:12    1:45    54    0   4599
aura      0%    65%    5:10    1:23    3:15   213    0   1991
typical Deck campaigns (40): won by attempt 1 8%, 2 43%, 3 78%

B1   PASS Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 30%, reaches 80%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 8%, by 3 78%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 30%; dice 35%, coin 45%, aura 0%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 213
```

Step 7 (spawn curve) is not needed: B1 passes, and B6 fails only on the Aura. Its ring kills only what reaches it, so the crowd piles up around the player (peak 213), yet it still reaches the boss in 65% of runs: a crowd the Aura survives, not a flood that kills it.

### Tool fix: the report runs with the JIT off

One in a few full reports still differed from the rest (strong Deck, seed 20). JIT-compiled maths can round differently from the interpreter, and when a loop gets compiled varies between processes. The report now runs interpreted (about a third slower, roughly two minutes), and six parallel reports came out identical. Benchmarks unchanged.

### Final

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     30%    80%    5:19    1:56    3:15    91    0   3518
dice     35%    50%    4:30    1:37    3:15   108    0   1987
coin     45%   100%    6:01    1:12    1:45    54    0   4520
aura      0%    65%    5:10    1:23    3:15   213    0   1991
typical Deck campaigns (40): won by attempt 1 8%, 2 43%, 3 78%

B1   PASS Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 30%, reaches 80%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 8%, by 3 78%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 30%; dice 35%, coin 45%, aura 0%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:56, evolves 3:15
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 213
```

B1, B2, B4, B5 and B7 pass. B3 and B6 fail on the Aura alone: it can't win the boss fight (step 5), and its crowd runs high without killing it (step 6). Both belong to the Aura design follow-up, not a number.

## Playtest round (2026-12-04)

First playtest after the pass, fresh save, Deck: evolved at 1:38, weapon and everything else maxed by 3:49, 10k chips before the boss and 27k after beating him (won by healing on level-ups once nothing was left to level). Also: the guardians die too fast, there are too many breakables, haste lasts too long and is a bit too fast, the player is too big and the enemies a bit small, and the Pit Boss's bullets leave no gaps to slip through.

### Tool: breakables and their drops in the sim

The sim had left out breakables, potions, the chip vacuum and power-ups, and they were most of the gap between the report and the playtest. The sim now runs the game's own spawner, drop rolls and pickups. Both bots walk to a crate or pickup within 320 px when it's safe (a bot change: a player goes for them). Two new benchmarks come from the playtest:
- **B8:** a strong run isn't fully built before the boss.
- **B9:** a strong first-try win's haul buys at most 15 plinko balls from a fresh save.

Same data as the pass's final report:

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     90%    95%    4:51    1:08    1:45    48    2   6506
dice     90%    90%    3:53    1:04    1:45    89    0   4686
coin     85%   100%    5:35    0:45    1:45    49  2.5   6573
aura      0%    80%    5:17    1:05    1:45   204    0   3783
typical Deck campaigns (40): won by attempt 1 57%, 2 98%, 3 100%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 90%, reaches 95%
B2   FAIL Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 57%, by 3 100%
B3   FAIL Weapon parity: each within 20 points of the Deck               deck 90%; dice 90%, coin 85%, aura 0%
B4   FAIL Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:08, evolves 1:45
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 1
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 204.5
B8   PASS Build (strong Deck): not fully built before 5:00 (median)      fully built 5:04
B9   FAIL Economy (strong Deck wins): haul buys <= 15 plinko balls       haul 6506 = 26 balls
```

Now it matches the playtest: the Deck maxes at 1:08, evolves at the first chest and wins 90%, and a win banks 26 balls' worth.

### Playtest changes, as asked

- Haste: 15 s at 1.5x → 7 s at 1.35x (its own `speedTime`; the damage power-up keeps 15 s).
- Breakables kept near the player: 8 → 5.
- Player: drawn at 1.25x instead of 1.5x, hit radius 8 → 7.
- Swarm enemies: drawn at 1.25x, hit radius x1.25 (grey 6 → 7.5, green 8 → 10, blue 10 → 12.5, red 13 → 16).
- Guardians: Croupier 600 → 1500 HP, Collector 1400 → 3500 (the sim still opens their chests on timers).
- Pit Boss: ring 22 → 16 bullets, fan 8 bullets over 44° → 5 over 52°, so there are gaps a 7 px player fits through.

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     95%    95%    4:24    1:09    1:45    48    1   5739
dice     90%    90%    4:52    1:08    1:45    91    0   4449
coin    100%   100%       -    1:09    1:45    56  0.5   5078
aura     80%    85%    4:45    1:07    1:45   182    0   3376
typical Deck campaigns (40): won by attempt 1 83%, 2 100%, 3 100%

B1   FAIL Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 95%, reaches 95%
B2   FAIL Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 83%, by 3 100%
B3   PASS Weapon parity: each within 20 points of the Deck               deck 95%; dice 90%, coin 100%, aura 80%
B4   FAIL Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 1:09, evolves 1:45
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 182
B8   PASS Build (strong Deck): not fully built before 5:00 (median)      fully built 6:51
B9   FAIL Economy (strong Deck wins): haul buys <= 15 plinko balls       haul 5746 = 26 balls
```

The Aura wins now: bigger enemies are easier to hit, and the fan no longer covers a player up close. Every weapon wins too often, and the Deck still maxes at 1:09: XP pacing is next.

### Pacing, difficulty and the casino

- XP: chips for the next pick 5 + 4n → 20 + 7n (`data/balance.lua`). The weapon card is always in the deal and gets taken first, so the base sets when the weapon maxes and the step sets when everything is built.
- Vault burst: red 3 / blue 10 / green 16 → blue 3 / green 8. With breakables in play it no longer carries the Deck.
- Swarm: spawn growth 0.8 → 0.95 per minute, the difficulty lever left once the boss had to stay fair to a person (below).
- Weapons under the slower XP: Dice damage 4.5 → 6, cooldown 1.6 → 1.25 s; Coin damage 8 → 7, cooldown 1.1 → 1.25 s; Aura damage 11 → 13.
- Casino: plinko 10 × 1.2^n → 20 × 1.4^n, with prizes about 1.25× bigger (+8 HP, +6%/+12% damage, ...); blackjack stake 25 → 50; a death keeps 75% of the haul instead of 50%. Steep prices let the first balls stay cheap while a big haul buys only a few more. Doubling the prizes would only have cancelled the prices; keeping more on death helps the player who is losing without helping the winner. 27k now buys 18 balls instead of 34, and 1.2k buys 9 instead of 17.

The boss lesson: the strong bot dodges perfectly every frame, so last round the boss was made dense enough to catch a perfect dodger, and that left a person no gaps. With gaps a 7 px player fits through, the strong bot never loses to him, even with a reaction delay (tried at 0.05–0.12 s: little change). So B1's win and reach rates are now equal, and difficulty comes from the run. A person will still lose some boss fights the bot wins.

```
weapon   win   boss   death   maxed evolved  peak   fb   haul
deck     40%    40%    3:23    2:05   never   145    0   1091
dice     40%    40%    3:46    2:29    3:15   119    0   2033
coin     55%    55%    3:34    2:08    3:15    92    0   3162
aura     40%    70%    4:59    1:52    3:15   261    0   1902
typical Deck campaigns (40): won by attempt 1 3%, 2 33%, 3 65%

B1   PASS Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%       wins 40%, reaches 40%
B2   PASS Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%   attempt 1 3%, by 3 65%
B3   PASS Weapon parity: each within 20 points of the Deck               deck 40%; dice 40%, coin 55%, aura 40%
B4   PASS Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00         maxes 2:05, evolves never
B5   PASS Filler (strong, all weapons): median fallback picks <= 3       median 0
B6   FAIL Flood (strong, each weapon): median peak alive <= 160          worst aura 261.5
B8   PASS Build (strong Deck): not fully built before 5:00 (median)      fully built never
B9   PASS Economy (strong Deck wins): haul buys <= 15 plinko balls       haul 4078 = 13 balls
```

B6 fails on the Aura alone, as before: its crowd runs high without killing it.

### Second look: armor and size (2026-12-04)

The playtest said the boss "does no damage". The bots can't show it: the strong bot took one boss hit in eight fights. The cause was Bouncer's Vest, a flat 1 off every hit per level. At level 5 that halved the spiral (10 → 5), cut the fan from 12 to 7 and the ring from 15 to 10, while a 30-damage touch only lost a sixth. A flat cut is worth most against the small, frequent hits the boss fires, so it is now a share: **6% per level, 30% at level 5**, never below 1.

The player is drawn at **1.15×** instead of 1.25×. The hitbox stays at 7: a 6.5 hitbox reshuffled which seeds survive (strong Deck 50%, typical by attempt 3 50%) without fixing anything the playtest raised.

Report after both: strong Deck wins 40%, reaches 40%, maxes 2:05; typical campaigns win by attempt 3 63%; B1–B5, B8 and B9 pass; B6 fails on the Aura alone (261), as before.

### Weapon slots (step 7a, 2026-12-05)

The back room's holsters add weapon slots 2 and 3; the sim carries several weapons (`opt.slots`, `opt.pool`,
`opt.ace`). Measured on the strong Deck, other weapons in the pool at Lv 1, 60 seeds unless noted:

| Rule | Slots 1 | Slots 2 | Slots 3 |
| --- | --- | --- | --- |
| Each weapon levels on its own (as first built) | 40% | 5–25% | 0–12% |
| Same, a bot that takes a new weapon only once the Deck is maxed and it joins at the Deck's level | — | 58% | 67% |
| **Weapons level together (shipped)**, the strong bot | 40% | 53% | 67% |
| Same, a bot that takes a new weapon the moment it's offered | — | 78% | 88% |

With levels on their own, a second weapon split the level cards: the Deck reached Lv 6 instead of 8 and the
bot took 2 passives instead of 5. Even an unlevelled Lv 1 die cost the Deck its pacing (25% wins). Levelling
together removes that trap: one weapon card raises every held weapon. The Sleeve Holster went from 750 to
2,500 chips since slot 2 is a big step. Ace in the Hole alone doesn't change the strong Deck's win rate (40%).

Open: an eager player with slot 3 wins nearly every run of the current difficulty. Worth a benchmark for a
holstered save once the rest of the tree (7b) is in, and maybe stronger late runs for players with slots.

Report after 7a (no cheats): unchanged from the second look above; single-weapon runs keep their rng order.

### Cheat values (step 7b, 2026-12-05)

Monte Carlo on the real board and wheel (a scratch script, not committed). Plinko in upgrade units per ball,
where 1 unit is what a normal bucket pays; 2,000 balls spread across the dropper, and the best single aim:

| Plinko cheats held | Spread aim | Best aim |
| --- | --- | --- |
| none | 1.01 | 1.04 |
| Magnet | 1.00 | 1.01 |
| + Bumper Pegs | 1.00 | 1.04 |
| + Gold Buckets | 1.04 | 1.14 |
| + Second Ball | ×2 per purchase | ×2 per purchase |

Magnet and Bumper Pegs don't add value: every bucket pays about one unit of its own stat. What they buy is
choice: the magnet lands the ball nearer the bucket you aimed at, so you pick which stat grows. Gold Buckets add
about 10% at the best aim. Second Ball is the only big one, a doubling at 18,000 chips; worth watching once
players reach it.

| Weighted Wheel level | Blessing | Curse |
| --- | --- | --- |
| 0 | 58% | 17% |
| 1 | 64% | 14% |
| 2 | 69% | 13% |
| 3 | 71% | 11% |
| 3 + Rip the Curses | 81% | 0% |

Slots, share of spins that pay a weapon while some are still locked (past the first spin, 2,400 spins each):
no cheats 43%, Held Reel 58%, Held Reel + Nudge (nudging every miss) 67%. Extra Reel adds 500 chips a spin.

Report after 7b (no cheats in the sim): unchanged; B6 still fails on the Aura alone.

### The circles (step 8, 2026-12-05)

The sim plays any circle (`sim.run({ circle })`), and a **descent** (`campaign.descent`) carries one save through
the circles as a typical player would: dice and coin already won at the slots, holsters bought the moment they're
affordable, blackjack then plinko between attempts, boss relics paid on first wins, at most 10 attempts a circle.
The report runs 30 descents with slot 3 and 30 without (circle 2 only).

**Circle numbers.** The spec's starting values (circle 2 HP ×2.2, speed ×1.1, damage ×1.3, mix a minute later)
killed every typical arrival in 1–2.5 minutes: 0 of 11 won circle 2 in 10 attempts. The mix shift is the big
lever; health and damage trim around it.

| | HP | Speed | Size | Damage | Mix | Typical arrivals won by attempt 2 / 5 |
| --- | --- | --- | --- | --- | --- | --- |
| Circle 2 | ×1.45 | ×1.05 | ×1.1 | ×1.15 | a minute later | 23% / 67% (B11 passes) |
| Circle 3 | ×1.2 | ×1.1 | ×1.2 | ×1.3 | two minutes later | 27% / 62% (B12 misses by-2 by two points) |

Circle 3's arrivals are bimodal: the strong ones win at once and the weak ones never do, so harder numbers move
both ends together. HP ×1.25–1.3 measured 34% / 61% on the same seeds: within noise of the current numbers.
Circle 3's swarm HP multiplier sits below circle 2's; the two-minute shift and the deep mix rows carry it.

**Slot 3 doesn't pay (B13 fails).** On the same arrival saves, circle 2 attempt 1 with 1, 2 and 3 slots:

| Circle 2 numbers | 1 slot | 2 slots | 3 slots |
| --- | --- | --- | --- |
| HP ×1.3, no shift | 17/30 | 20/30 | 20/30 |
| HP ×1.1, shifted | 7/30 | 15/30 | 14/30 |
| HP ×2.0, no shift | 10/30 | 8/30 | 13/30 |
| HP ×2.5, no shift | 1/30 | 7/30 | 2/30 |

Slot 2 matters once the mix shifts; slot 3 doesn't, at any health level tried. The third weapon joins at Lv 1 and
costs a pick, and typical deaths come from the crowd and bullets, not too little damage. Saving 15,000 chips for the
Hidden Holster also cost the plinko upgrades: campaigns that saved for it lost circle 2 more often than ones that
spent on plinko (9–10 of 15 by attempt 5, against 16 of 16). In the full report's descents the median player holds
2 slots in circles 2 and 3. Making slot 3 matter (a cheaper holster, extra weapons joining at the others' level, or
circles that gate on damage) is a back-room balance decision, left open.

**Holstered, circle 1 (B10, measured).** A typical player from a fresh save with three slots and dice and coin:
wins 20%, reaches the boss 25%. The strong bot with three slots won 5 of 6.

**Second Ball and income per circle.** Winning hauls from the descents (the Wallet included once held), and the
plinko balls each buys from a fresh board: circle 1 5,837 (14 balls), circle 2 11,161 (16), circle 3 15,705 (17).
Plinko prices grow, so a deeper haul buys only a few more balls; Second Ball (18,000 chips) doubles each one. A
circle 3 player who owns it gets roughly 34 balls' worth from a win, about 2.4 times a circle 1 win. Worth watching
if circle 3 farming outpaces the back room.

**The Aura's crowd (B6 passes).** Ring radius 44 → 88 and a hit every 0.5 s instead of 0.6 (40 seeds: median peak
256 → 150, wins 15 → 12, reaches the boss 23 → 12; it wins every boss fight it reaches). In the full report: peak
152, wins 25% (Deck 40%, B3 passes).

Full report after step 8: B1–B6, B8–B11 pass; B12 misses by-2 by two points (27%); B13 fails (slot 3, above).
Circle 1's numbers are unchanged from step 7b.

### Slot 3 behind Lady Luck (2026-12-06)

The Hidden Holster (15,000) now needs circle 2's boss beaten (`requiresWin = 2`); B13 compares circle 3 with and
without slot 3. Full report afterwards: B1–B11 pass; B12 is unchanged (circle 3 by attempt 2: 27%, limit 25%);
**B13 fails: with 62%, without 62%.**

That B13 number measures almost nothing: only 2 of 26 circle 3 arrivals ever held slot 3. The descent spends every
chip on plinko between attempts (no saving up), and a circle 2 win pays about 11,000, so it never has 15,000 at once.

The direct measure, from the same 26 arrival saves (descent seeds 1–30, circle 3 attempt 1, 3 runs each, Deck):

| | 2 slots | 3 slots |
| --- | --- | --- |
| Circle 3 first runs won | 12 of 78 (15%) | 13 of 78 (17%) |

So the gate removes the early savings trap, but a third weapon still adds nothing in circle 3: it joins at its own
start level (Lv 1 for most), costs a pick, and typical deaths still come from the crowd and bullets. Options left
(not level sync, ruled out by the user): circles that test damage (bosses with a timer, tankier waves), a stronger
reward on the holster itself, or accepting slot 3 as a late reward and making B13 "measured" like B10.
