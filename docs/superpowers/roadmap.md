# Soulstakes roadmap

The build order, from the game design doc's steps. Each step gets a spec in `specs/` and a plan in `plans/`.

## Done

| Step | What | Spec |
| --- | --- | --- |
| 1–3 | Milestone 1: the run → plinko → run loop | `specs/2026-12-01-milestone-1-design.md` |
| — | Audio and feel | `specs/2026-12-01-audio-feel-design.md` |
| 4 | Enemy tiers, chip denominations, blackjack, the casino room | `specs/2026-12-01-step-4-tiers-blackjack-design.md` |
| 5a | Roulette spin, the Pit Boss, gold chip, double or nothing | `specs/2026-12-02-boss-roulette-design.md` |
| 5b | Slots, three new weapons, starting-weapon choice, relics | `specs/2026-12-02-slots-weapons-design.md` |
| 6a | The arena: bounded map, breakables, vaults, cursed slot machines | `specs/2026-12-02-arena-design.md` |
| 6b | Lair guardians, chests, aim styles | `specs/2026-12-02-lairs-chests-design.md` |
| — | Art and feel: title, intro, player sprite, main menu, casino floor | PRs #11, #12, #13 |

## Next

1. **6c — Passives and weapon evolutions.** Five passive slots, eight passives, an evolution per weapon from
   chests, weapon and passive cards and loadout rows told apart, locked weapon slots shown.
   Spec: `specs/2026-12-03-passives-evolutions-design.md`.
2. **Balancing pass.** Benchmarks and automated balance runs, then tuning: the late-run flood, the level 1
   boss, the gambling rewards (blackjack first). Notes so far: `backlog/balancing.md`. Done after 6c, so the
   evolutions are part of what gets balanced.
3. **Step 7 — The back room and peeking.** The casino's cheats. Weapon slots 2 and 3 (3 at most) unlock here:
   the coveted unlock.
4. **Step 8** — see the game design doc (not written up in this repo yet).
5. **Step 9 — Juice pass.** A full round of polish on game feel.
