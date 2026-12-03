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
| 6c | Passives and weapon evolutions: 5 passive slots, 8 passives, an evolution per weapon from chests, weapon and passive cards and loadout rows, locked weapon slots | `specs/2026-12-03-passives-evolutions-design.md` |
| — | Balancing pass: a headless sim and benchmark report (`luajit tools/balance/report.lua`), then vaults, weapons, boss patterns and the casino tuned to it; blackjack caps at Lv 3 | `specs/2026-12-03-balancing-design.md` |

## Next

1. **The Aura against the boss.** The boss's aimed fan kills a melee weapon about 14 s into the fight, at any
   Aura numbers, so the Aura can't win (benchmark B3; B6 fails on it too, from the crowd a ring piles up). It needs a design answer: an Aura rework, or a
   boss pattern that leaves room up close. See the tuning log in `backlog/balancing.md`.
2. **Step 7 — The back room and peeking.** The casino's cheats. Weapon slots 2 and 3 (3 at most) unlock here:
   the coveted unlock.
3. **Step 8** — see the game design doc (not written up in this repo yet).
4. **Step 9 — Juice pass.** A full round of polish on game feel.
