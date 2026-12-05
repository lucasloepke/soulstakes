# Step 7b — The rest of the cheat tree: plinko, slots and roulette

Part 2 of step 7. Part 1 (`2026-12-05-back-room-design.md`) built the back room, the fixer, talking
characters, the "you" branch and the blackjack branch, and left the plinko, slots and roulette branches as dark
"SOON" stubs. This part fills them in, and the devil starts noticing that you cheat.

## Intent

The game design doc: "Cheats are the main lever. Base odds start slightly stingy; each cheat improves an outcome
distribution. Back-room prices set how fast that happens." Each branch rigs one game, and each cheat should be
something you can see working the next time you play that game: a magnet on the board, wider wedges on the
wheel, a fourth reel.

## What the user decided

- The slots stay as they are: the result is decided when you pull the lever and the reels show it. Slots cheats
  act on the odds and the prize, each with a reel-flavoured look (option A). Rebuilding the slots into real reels
  was turned down.
- The Sleeve Holster stays at 2,500, though the design doc wants it cheap.
- The cheat list and prices below, as proposed.

## Approaches

- **Cheats as data nodes, each game checks for its cheats (picked).** The 7a pattern: `data/cheats.lua` holds
  the nodes, `src/game/cheats.lua` answers `level`/`has`, and each game's pure module takes the cheat levels it
  needs. One way to buy, draw and save every cheat.
- Slots rebuilt into real reels so hold and nudge act literally. Turned down (above).
- A generic "modifier" system that every game reads. Rejected: three games with different shapes (physics, a
  decided result, a weighted pick); a shared system would be more code than the ten cheats.

## The cheats

| Branch | Cheat | Effect | Cost | Requires |
| --- | --- | --- | --- | --- |
| plinko | Magnet | The ball drifts toward the spot you aimed at, so aiming matters | 1,500 | — |
| plinko | Bumper Pegs | Two extra pegs low on the board kick balls out toward the gold edge buckets | 4,000 | Magnet |
| plinko | Gold Buckets | Buckets 2 and 8 turn gold and pay double | 9,000 | Bumper Pegs |
| plinko | Second Ball | Every ball you buy drops a free second one beside it | 18,000 | Gold Buckets |
| slots | Held Reel | A weapon is guaranteed every 2 spins instead of 3 | 2,000 | — |
| slots | Nudge | Once a spin, a spin that didn't pay a weapon can be nudged into one reroll | 5,000 | Held Reel |
| slots | Extra Reel | A fourth reel: every spin also pays a chip prize | 10,000 | Nudge |
| roulette | Weighted Wheel (3 levels) | Blessing wedges are wider: +25% of their width a level | 1,500 / 4,000 / 9,000 | — |
| roulette | Re-spin | Once a run, spin the wheel again before you take the result | 6,000 | Weighted Wheel |
| roulette | Rip the Curses | Cold Deck and Lead Boots come off the wheel | 12,000 | Re-spin |

**Plinko.**
- Magnet: a gentle horizontal pull on a falling ball toward the dropper's x, strongest near the top and fading
  to nothing by the last rows, so the ball still bounces but lands nearer where you aimed. A small magnet is
  drawn on the dropper.
- Bumper Pegs: two pegs near the bottom, one above each edge bucket's inner side, angled so a ball hitting one
  goes outward. Drawn gold.
- Gold Buckets: buckets 2 and 8 are drawn gold like the edges and pay twice their amount.
- Second Ball: one purchase, two balls, the second dropped a little to one side, both paying. The price is per
  purchase as now.
- Plinko's text ("Gold edge buckets pay double") reflects what's bought.

**Slots.**
- Held Reel: the pity count drops from 3 to 2. The pity hint on the screen shows the new count. While a weapon is
  owed, the first reel shows a "HELD" tag.
- Nudge: after a spin that didn't pay a weapon (or the jackpot), a NUDGE button appears; pressing it rerolls the
  whole result once. The rolled result is applied to the save only once you take it or nudge: the first result
  is shown, and nudging swaps it for the reroll (the first is not applied). Leaving the screen takes the shown
  result. One nudge per spin; the second result stands.
- Extra Reel: a fourth reel always lands on a chip and pays a chip prize on top of the result (500 chips, the
  same as a chips result).

**Roulette.**
- Weighted Wheel: each blessing wedge's width is weighted `1 + 0.25 × level`; curses and pairs stay at 1. The
  pick is weighted the same way, and the wheel is drawn with those widths, so what you see is the real odds.
- Re-spin: once a run, while the result is shown, a "SPIN AGAIN" prompt; the second result stands.
- Rip the Curses: wedges with kind "curse" are left off the wheel. Pairs stay.

## The devil notices

Flavour only, no mechanical effect (the design doc's "The devil watches"). The number of cheat levels bought
sets his mood: 0 none, 1–3 suspicious, 4–8 annoyed, 9+ furious. Coming back to the floor after buying a cheat,
his bark comes from his mood's lines (7a has one set). At annoyed and above he also mutters now and then while
you stand on the floor (every 25–40 s). His lines live in `data/dialogue.lua`.

## Also

- The fixer gets a line or two about the new branches (buying one, the stubs gone).
- Every new cheat gets a 16×16 icon; the tree's branches get their nodes laid out from the stubs' positions out.
- The tree screen must still fit: 3 branches of 3–4 nodes plus the existing ones.

## My calls (not discussed)

- Prices: plinko and roulette start at 1,500 like Lined Pockets; slots cheats start at 2,000 since gold chips
  are rare and slots cheats pay less often; the last node of each branch is a long savings goal.
- Nudge rerolls the whole result rather than one reel: the reels are a picture of a decided result.
- The pity and weapon rules, the first-spin weapon, and the jackpot stay as they are.
- Double-or-nothing cheats wait (the design doc's "bigger multiplier or safety net").
- Measurement: a quick Monte Carlo per table, so no cheat pushes a table far past the others in value per chip.
  Plinko: upgrade value per chip with each cheat. Roulette: blessing share by level. No new benchmark in the
  report.

## Non-goals

Double-or-nothing cheats. Real reels. Loadout slots 4 and 5. The devil changing anything but his lines.
Rebalancing runs for cheats.

## Left to the builder

Magnet strength, bumper peg placement, the drawing of the new board pieces, wheel and reels, icons, all lines,
sounds, the tree layout.
