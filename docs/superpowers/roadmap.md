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
| 7a | The back room: the first slots spin pays a weapon and opens a door on the casino floor; the fixer and talking characters; the cheat tree's "you" branch (weapon slots 2 and 3, Lined Pockets, Ace in the Hole) and blackjack branch (Peek, Marked Deck, Card Swap) | `specs/2026-12-05-back-room-design.md` |
| 7b | The rest of the cheat tree: plinko (Magnet, Bumper Pegs, Gold Buckets, Second Ball), slots (Held Reel, Nudge, Extra Reel) and roulette (Weighted Wheel, Re-spin, Rip the Curses); the devil's mood follows your cheating | `specs/2026-12-05-cheat-tree-rest-design.md` |

## Next

1. **The Aura's crowd.** The Aura now wins as often as the Deck (B3 passes), but its crowd still runs high (B6
   fails on it alone). See the tuning log in `backlog/balancing.md`.
2. **Step 8** — see the game design doc (not written up in this repo yet).
3. **Step 9 — Juice pass.** A full round of polish on game feel.
