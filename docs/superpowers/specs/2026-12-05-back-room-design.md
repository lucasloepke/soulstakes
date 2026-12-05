# Step 7a — The back room, the fixer, and talking characters

Step 7 is split in two. This is part 1: the back room behind the casino floor, its cheat tree (the "you" branch
and the blackjack branch), the fixer who sells it, and a way for characters to talk. Part 2 adds the plinko,
slots and roulette branches.

## Intent

The design doc's back room is where the player stops being the devil's victim and starts cheating him. It must
feel like a secret: a door that was always there, a shady man who's been waiting for someone like you. Talking
characters give the casino a voice; the fixer is the first, the devil gets a few lines too.

## What the user decided

- Split step 7: part 1 is the back room, the tree's screen and shop, the "you" branch and blackjack peeking.
- The first slots spin silently always pays a weapon (no new text on the slots screen).
- Finishing that spin opens the back room. The shop lives in the casino: the fixer leans out of a door and calls
  "Hey! Psst!".
- Characters talk: speech bubbles over heads, and conversations in a box with a portrait.
- The fixer: a shady old guy who has been stuck in hell's casino a long time. Mysterious, demands payment up
  front, sees potential in the player.

## Approaches

- **A door on the casino floor to a back-room screen (picked).** The floor stays the hub; the room gets its own
  screen with space for a big tree.
- The tree drawn over the casino floor. Rejected: no room for a tree that grows in part 2, and the room stops
  feeling hidden.
- The back room as a main-menu item. Rejected: the doc says it's behind the casino floor, and a menu item isn't
  a secret.

## The design

**Unlock.** `slots.spin` pays a weapon on a save's first spin while any weapon is locked. The back room is open
once `save.slots.spins >= 1`. The first time the casino floor opens after that, the door creaks open, the fixer
leans out and calls "Hey! Psst!" then "Over here." The door becomes a fourth stop on the floor.

**Talking.** One system, two forms:
- Bubbles: a short line over a character, typed out, held, faded. The game keeps going.
- Conversations: a box along the bottom with the speaker's portrait and name; text types out with voice blips;
  confirm finishes the line or moves on. Lines live in data (`data/dialogue.lua`), speakers in
  `data/speakers.lua`.

The fixer talks when you first meet him (a short introduction), when you buy, when you can't afford something,
and when you come back. On the floor he says "Psst." now and then when you can afford something. The devil
barks from his window when you come back to the floor after buying a cheat.

**The cheat tree.** Nodes are data (`data/cheats.lua`): id, branch, name, description, cost per level, max
level, what it requires, and its place on the screen. Bought levels are saved in `save.cheats`. Nodes show once
their requirement is bought; the next ones show as "?" so you can see the tree goes on. Part 2's branches show
as dark stubs.

| Node | Branch | Effect | Cost | Requires |
| --- | --- | --- | --- | --- |
| Sleeve Holster | you | weapon slot 2 | 2,500 | — |
| Lined Pockets (3 levels) | you | death keeps +5% a level (75% → 90%) | 1,500 / 4,000 / 9,000 | — |
| Ace in the Hole | you | once a run, survive a killing blow at half HP and blast nearby enemies back | 6,000 | Sleeve Holster |
| Hidden Holster | you | weapon slot 3 | 15,000 | Sleeve Holster |
| Peek | blackjack | see the dealer's face-down card | 1,200 | — |
| Marked Deck | blackjack | see your next card before you hit | 3,500 | Peek |
| Card Swap | blackjack | once a hand, swap one of your cards for the next card | 8,000 | Marked Deck |

**Extra weapon slots in a run.** Every run starts with one weapon. While a slot is free, the level-up deal can
offer your other unlocked weapons as "NEW" cards; one starts at its blackjack level. Weapons level together:
the deal's one weapon card ("Every Weapon" once you hold two) raises each weapon that isn't maxed. Each evolves
on its own (a chest evolves the first one that's ready). The loadout's weapon row fills left to right.

Why together: measured with each weapon levelling on its own, a second weapon made runs worse (strong Deck 40% →
5–25%), because it split the level cards the first weapon needed and a Lv 1 weapon adds little. Levelling
together makes every slot a gain (see the tuning log in `backlog/balancing.md`).

## My calls (not discussed)

- Death keep starts at 75% (last round's value) and the tree raises it to 90%, rather than dropping back to the
  doc's 50%: a fresh save's first runs were tuned at 75%.
- Weapon slots stay at 3 at most, as built, not the doc's 5.
- Prices: slot 2 at 2,500 (raised from 750 once slots measured strong) is about a won run; slot 3 at 15,000 is a
  long savings goal.
- The devil's barks and the fixer's floor "Psst." are this step; the devil reacting to how much you've cheated
  over time is later.
- The sim learns to carry several weapons so slot 2 and 3 can be measured; no new benchmark yet.
- Weapons level together (above), changed from "each on its own" after measuring.

## Non-goals

Plinko, slots and roulette branches (part 2). Double or nothing cheats. Story beyond the fixer's introduction.
Voice acting. Rebalancing for three weapons beyond a first measurement.

## Left to the builder

All wording of lines, the art for the door, the fixer and his portrait, node icons, the room's look, sounds.
