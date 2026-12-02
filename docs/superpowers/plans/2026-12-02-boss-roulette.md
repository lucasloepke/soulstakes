# Plan — Step 5a: roulette, boss, gold chip, double or nothing

Spec: `docs/superpowers/specs/2026-12-02-boss-roulette-design.md`. Executed inline, test-first for pure logic.

1. Roulette: `data/roulette.lua` (12 wedges), `src/game/roulette.lua` (pick, wheel angles, apply);
   `stats.compute` takes the wedge. Overlay `src/run/roulette_spin.lua`.
2. Boss: tier `boss` + kind `pit_boss` in `data/enemies.lua` (never in the swarm mix), patterns in
   `src/game/boss_patterns.lua` tuned by `data/boss.lua`, placeholder `pit_boss` and `chip_gold` sprites.
   Enemy manager gains rate/pick overrides (the trickle) and `clear`; bullets gain `clear`.
3. Double or nothing: `src/run/bet_offer.lua`; `economy.bank(..., bet)`; save gains `goldChips` and bet/boss stats.
4. Run scene phases `spin → fight → offer → boss → victory`; HUD shows the modifier, BOSS clock, bet tag and
   boss bar; run end shows roulette, bet and gold chips. Debug F4 (boss to 1 HP) and F7 (force wedge), `--wedge`.
5. Verified with dev screenshots: spin, landed, offer, boss fight, spiral phase, run end.

## Review focus

- `src/scenes/run.lua` phase flow: the offer firing exactly once, level-ups queued across the offer, the boss
  reference after the pool releases it, victory finishing once.
- Settlement in `run_end` and `economy.bank` for all four outcomes.
- Boss balance (2500 HP vs roughly 50–90 card DPS at 5:00) is untested by play.
