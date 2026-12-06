# Slot 3 behind Lady Luck — design (short)

## Why

In the sim a third weapon slot wins circle 2 no more often than two (B13 fails), and saving 15,000 chips for the
Hidden Holster early costs the plinko upgrades, so players who save for it do worse. Slot 3 becomes a reward for
beating circle 2. Players can't fall into the savings trap early, and slot 3 becomes part of the late game. Then we
measure whether it helps in circle 3.

## Goals / non-goals / anti-goals

- Goal: the Hidden Holster can't be bought until circle 2's boss (Lady Luck) has been beaten.
- Goal: B13 measures slot 3 where it can now exist: circle 3.
- Non-goal: making slot 3 stronger. Its price stays 15,000; weapons still join at their own start level.
- Anti-goal: an extra weapon joining at the held weapons' level (ruled out by the user: "the weapon you get should not
  join your other weapon levels").
- Anti-goal: taking slot 3 away from a save that already bought it.

## Approaches

1. **A boss-win requirement on the cheat node** (picked): a new `requiresWin = 2` field on `hidden_holster` in
   `data/cheats.lua`; `cheats.status` returns `"locked"` until `save.circle.wins[2] > 0`. One rule, used by the screen
   and the sim alike.
2. Unlocking the node as part of Lady Luck's first-win payout: mixes the back room into the boss relic flow and needs a
   save flag; rejected.
3. Hiding the node entirely until the win: the player wouldn't see what to work toward; rejected.

## Design

- **Rules** (`src/game/cheats.lua`): `status` returns `"locked"` when `n.requiresWin` and circle `requiresWin` has no
  wins (checked after the existing `requires`). `buy` already refuses a locked node. A node already bought is `"max"`
  before the gate is checked, so old saves keep it.
- **Back room** (`src/scenes/backroom.lua`): once the Sleeve Holster is owned, the Hidden Holster shows in full,
  dimmed, with its price greyed. The info panel's footer reads "Beat Lady Luck first" (the boss's name taken from
  circle 2's data, not hard-coded). Trying to buy plays the fixer's existing `locked` line.
- **Sim**: `campaign.spend` already tries the holster each time and `cheats.buy` fails while locked, so the bot doesn't
  save up for it. No change beyond the gate.
- **B13** (`tools/balance/benchmarks.lua`): "Without slot 3, circle 3 won by attempt 5 >= 15 points less", comparing
  `R.descent` and `R.noSlot3` at circle 3. `report.lua`'s no-slot-3 descents run 3 circles instead of 2.
- **Tests**: the gate (locked before the win, open after, already-owned kept), buying while locked fails, and B13 reads
  circle 3.

## Left to the builder

- How the boss name for the footer is looked up (circle data → enemy name).
- Updating `docs/superpowers/backlog/balancing.md` and the roadmap with the new B13 result.
