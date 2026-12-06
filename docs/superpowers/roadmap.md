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
| 8 | Circles 1 to 3 (the Pit, the Velvet Room, the Buffet), each with its own swarm, look, music and boss (the Pit Boss, Lady Luck, the Whale); boss relics (Keyring, Favor, Wallet) on a circle's first win; the circle pick, the opening story and circle intro panels; circles balanced by descents in the sim; the Aura's crowd (B6) | `specs/2026-12-05-circles-design.md` |

## Next

1. **Step 9 — Juice pass.** A full round of polish on game feel. Done so far (2026-12-06): the level select
   (relic held, wins, ??? for locked circles), the menu's hellfire backdrop and the casino's plush one
   (`specs/2026-12-06-level-select-design.md`); each circle its own floor, wall, light and drifting air
   (`specs/2026-12-06-circle-looks-design.md`); doors thump; the vault is a safe you crack, the chest is redrawn
   (`specs/2026-12-06-safe-and-chest-design.md`). The rest of the game's feel is still open.
2. **Slot 3's worth.** The Hidden Holster now waits for Lady Luck (2026-12-06), which removes the early savings trap.
   A third weapon still wins circle 3 no more often than two (15% vs 17% on the same saves; B13 fails). Making it
   matter (damage-testing circles, or a stronger holster) or accepting it is the open call; see `backlog/balancing.md`.